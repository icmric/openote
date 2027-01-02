// Notebooks on an Openote Server: the servers this device is on, joining and
// sharing, who is asking to join, and the teams in the sidebar.
part of '../app_state.dart';

extension AppServers on AppState {
  /// Servers whose setup has not finished, kept on this device from before
  /// the first change was made in the hosting account.
  PendingServers get _pending => PendingServers(_repo.workspaceDir.path);

  List<PendingServer> pendingServers() => _pending.load();

  Future<void> savePendingServer(PendingServer p) async {
    await _pending.save(p);
    _changed();
  }

  Future<void> removePendingServer(String id) async {
    await _pending.remove(id);
    _changed();
  }

  bool isServerNotebook(String nb) => _repo.getSetting(AppState._serverKey(nb)) is Map;

  /// What this person may do in server notebook [nb] (`read`, `write` or
  /// `manage`), as the server last said; null when it is not one, or not
  /// known yet.
  String? serverLevel(String nb) {
    if (!isServerNotebook(nb)) return null;
    final dir = notebookLogDir(nb);
    return dir == null ? null : ServerNotebookState.load(dir).level;
  }

  String _archiveKey(String org) => 'serverArchiveAuto.$org';

  /// The folder copy kept for [org] (docs/server/05 §8b), or null when off.
  ArchiveAuto? archiveAuto(String org) =>
      ArchiveAuto.fromJson(_repo.getSetting(_archiveKey(org)));

  /// Turns the copy in a folder on for [org] and returns the key the files
  /// are locked with, to show once. The same key is kept here so each night's
  /// copy can be made without asking; losing this device's copy of it is why
  /// the person is told to keep their own.
  Future<String> startArchiveCopies(ServerAccount a, String folder) async {
    final key = newRecoveryCode();
    _repo.setSetting(
        _archiveKey(a.org), ArchiveAuto(folder: folder, key: key).toJson());
    _watchArchiveCopies();
    unawaited(runArchiveCopies());
    _changed();
    return key;
  }

  void stopArchiveCopies(String org) {
    _repo.setSetting(_archiveKey(org), null);
    _changed();
  }

  void _watchArchiveCopies() {
    if (_archiveTimer != null || _disposed) return;
    _archiveTimer = Timer.periodic(
        const Duration(minutes: 30), (_) => unawaited(runArchiveCopies()));
    _archiveSoon =
        Timer(const Duration(minutes: 2), () => unawaited(runArchiveCopies()));
  }

  /// Keeps how a copy went, unless it was turned off or set up anew while it
  /// was being saved: that choice is newer than this one.
  void _keepArchive(String org, ArchiveAuto was, ArchiveAuto now) {
    if (_disposed || archiveAuto(org)?.key != was.key) return;
    _repo.setSetting(_archiveKey(org), now.toJson());
  }

  /// Saves a copy for every server whose copy is due. A problem (the folder
  /// gone, the server away) is kept for the window to say, never thrown.
  Future<void> runArchiveCopies() async {
    if (_disposed || _archiving) return;
    _archiving = true;
    try {
      for (final a in _serverAccounts.values.toList()) {
        final cur = archiveAuto(a.org);
        if (cur == null || !a.isAdmin || a.state != JoinState.approved) continue;
        final now = DateTime.now();
        if (!archiveDue(cur, now)) continue;
        try {
          await saveArchiveCopy(
              call: a.manage,
              setting: cur,
              orgName: a.orgName,
              now: now);
          _keepArchive(
              a.org,
              cur,
              cur.copy(
                  lastAt: now.millisecondsSinceEpoch, clearProblem: true));
        } on ServerProblem catch (e) {
          _keepArchive(a.org, cur, cur.copy(problem: e.code));
        } on FileSystemException {
          _keepArchive(a.org, cur, cur.copy(problem: 'folder'));
        }
      }
    } finally {
      _archiving = false;
      if (!_disposed) _changed();
    }
  }

  /// For the screenshots: requests without a server.
  @visibleForTesting
  set debugJoinAsks(List<JoinAsk> asks) => _joinAsks = asks;

  /// Who is waiting to be let into a notebook this person shares and has
  /// here, oldest first, less any set aside with Not now.
  List<JoinAsk> get joinAsks => [
        for (final a in _joinAsks)
          if (!_joinAsksHidden.contains(a.request.id)) a
      ];

  /// For the screenshots and tests: blocks without a server.
  @visibleForTesting
  set debugBlockAlerts(List<BlockAlert> alerts) {
    _blockAlerts = alerts;
    _changed();
  }

  /// Servers this person runs where someone guessed at codes until they were
  /// blocked, that they have not put away yet.
  List<BlockAlert> get blockAlerts => [
        for (final a in _blockAlerts)
          if (a.block.at.millisecondsSinceEpoch > _blocksSeen(a.account.org)) a
      ];

  String _blocksSeenKey(String org) => 'serverBlocksSeen.$org';

  int _blocksSeen(String org) {
    final v = _repo.getSetting(_blocksSeenKey(org));
    return v is int ? v : 0;
  }

  /// Put the card away. Kept, so it does not come back when the app opens
  /// again; a later block shows a new one.
  void dismissBlockAlert(BlockAlert a) {
    _repo.setSetting(
        _blocksSeenKey(a.account.org), a.block.at.millisecondsSinceEpoch);
    _changed();
  }

  /// Lift the blocks on networks at [a]'s server. False when it could not be
  /// reached or refused; the card stays.
  Future<bool> liftBlocks(BlockAlert a) async {
    try {
      await a.account
          .manage('POST', '/api/v1/org/limits/clear', body: a.block.liftBody);
    } on ServerProblem {
      return false;
    }
    dismissBlockAlert(a);
    return true;
  }

  /// The newest block at a server this person runs, or null.
  Future<BlockAlert?> _blockAt(ServerAccount a) async {
    if (!a.isAdmin) return null;
    try {
      final got = ServerBlocks.fromJson(await a
          .manage('GET', '/api/v1/org/limits')
          .timeout(const Duration(seconds: 15)));
      return got.blocks.isEmpty
          ? null
          : BlockAlert(a, got.blocks.first, got.open);
    } on Object catch (e) {
      // A server from before this says not found: nothing to tell.
      if (e is! ServerProblem && e is! TimeoutException) {
        debugPrint('[openote/server] blocks: $e');
      }
      for (final x in _blockAlerts) {
        if (x.account.org == a.org) return x;
      }
      return null;
    }
  }

  void _watchJoinAsks() {
    if (_joinAskTimer != null || _disposed) return;
    _joinAskTimer =
        Timer.periodic(AppState.joinAskEvery, (_) => unawaited(refreshJoinAsks()));
    scheduleMicrotask(() => unawaited(refreshJoinAsks()));
  }

  /// Let [ask]'s person in, or decline them. False when the server could not
  /// be reached or refused; the card stays.
  Future<bool> answerJoinAsk(JoinAsk ask, bool yes) async {
    try {
      await NotebookSharing(ask.account, ask.notebook)
          .answer(ask.request.id, yes);
    } on ServerProblem {
      return false;
    }
    _joinAsks = [
      for (final x in _joinAsks)
        if (x.request.id != ask.request.id) x
    ];
    _changed();
    return true;
  }

  /// Not now: the card goes on this device until the app opens again. The
  /// request still waits in Share.
  void hideJoinAsk(JoinAsk ask) {
    _joinAsksHidden.add(ask.request.id);
    _changed();
  }

  /// What to fill in when a server asks for a name: this device's own name
  /// when it has a real one (ideapad), otherwise nothing. A name given on one
  /// server is not copied to the next: a person may want a different one
  /// there, and a name from an old device must not follow them around.
  String get serverPersonName {
    // The name typed in Settings first (what other people see this device as),
    // otherwise the system's own name, which is also what Settings starts with.
    final typed = _repo.getSetting(AppState._typedComputerNameKey) as String?;
    if (typed != null && typed.trim().isNotEmpty) return typed.trim();
    try {
      return DeviceLabels.hostLabel(Platform.localHostname) ?? '';
    } catch (_) {
      return '';
    }
  }

  ServerAccount? _serverAccount(String org) {
    final have = _serverAccounts[org];
    if (have != null || _serverAccountsRead) return have;
    serverAccounts();
    return _serverAccounts[org];
  }

  /// The server [account] moved: carry on at [address] once it has proved it
  /// is the same organisation (see [ServerAccount.changeAddress]). Every
  /// connection of this server's notebooks is closed first (each sends what
  /// it still holds unsent, which stays in the notebook's own log whatever
  /// happens) and made again, at the new address, the next time it is
  /// needed. Throws [ServerProblem]; nothing changes then.
  Future<void> changeServerAddress(
      ServerAccount account, String address) async {
    final mine = [
      for (final nb in _serverBridges.keys.toList())
        if ((_repo.getSetting(AppState._serverKey(nb)) as Map?)?['org'] == account.org)
          nb
    ];
    for (final nb in mine) {
      await _dropServerBridge(nb);
    }
    await account.changeAddress(address);
    _changed();
  }

  /// The bridge of server notebook [nb], made the first time it is asked for.
  ServerBridge? _serverBridgeFor(String nb) {
    final have = _serverBridges[nb];
    if (have != null) return have;
    final raw = _repo.getSetting(AppState._serverKey(nb));
    if (raw is! Map) return null;
    final org = raw['org'];
    final notebook = raw['notebook'];
    if (org is! String || notebook is! String) return null;
    final account = _serverAccount(org);
    if (account == null) return null;
    // A notebook moved to a server keeps its own folder (14 §3.4); one
    // brought in from a server lives in the account's folder.
    final String dir;
    try {
      dir = notebookLogDir(nb) ?? account.notebookDir(notebook);
    } on ServerProblem {
      return null;
    }
    return _serverBridges[nb] = ServerBridge(
      link: AccountLink(account),
      notebook: notebook,
      logDirPath: dir,
      serverDevice: account.device,
      ownDevice: localDeviceId,
      onArrived: () {
        if (_disposed) return;
        unawaited(() async {
          await syncPull(nb);
          // A pull can write this device's own edits: the open page's, put
          // together with what arrived. Sent now; left for the next edit,
          // both people typing in one box were left with different words.
          if (!_disposed) await _serverBridges[nb]?.push();
        }());
      },
      onChanged: () {
        if (_disposed) return;
        _heldPageCache.remove(nb);
        _invalidateSyncStatus();
        _changed();
      },
      onPresence: () {
        if (!_disposed) presenceTick.value++;
      },
      holdOwnLog: () => _holdOwnLog(nb),
      releaseOwnLog: (seq) => _releaseOwnLog(nb, seq),
    );
  }

  /// **This device's own log, written in from the server** (a notebook moved
  /// there from a cloud folder this device had written in; see
  /// `ServerInbox.adopting`). Nothing may append to that log meanwhile, so no
  /// recorder is open on it, exactly as during an import. Refused when the
  /// open recorder has written anything, or an import holds the files.
  bool _holdOwnLog(String nb) {
    if (_disposed || _importingNotebooks.contains(nb)) return false;
    final r = _recorders[nb];
    if (r != null && r.lastWritten.seq > 0) return false;
    _importingNotebooks.add(nb);
    _recorders.remove(nb);
    return true;
  }

  /// The log now ends at [seq]: remember that, as an import does, so the
  /// next recorder does not take the new lines for another writer's; open it
  /// again; and have the next pull write what those lines changed into the
  /// container, which never had them.
  Future<void> _releaseOwnLog(String nb, int seq) async {
    rememberImportedSeq(nb, seq);
    // A replay that started before the hold read the log as it was: let it
    // finish and be thrown away (it lost the race while the hold stood).
    final inFlight = _recorderWarms[nb];
    if (inFlight != null) {
      try {
        await inFlight;
      } on Object catch (_) {}
    }
    _importingNotebooks.remove(nb);
    _recorders.remove(nb);
    _invalidateSyncStatus();
    if (_disposed) return;
    final r = await warmRecorder(nb);
    r?.ownLogArrived();
  }

  /// Keep a live connection for the open server notebook only: one socket per
  /// open notebook (docs/server/06 §4). Others catch up when they are opened.
  void _followServerNotebook(String open) {
    for (final e in _serverBridges.entries) {
      if (e.key != open) unawaited(e.value.stop());
    }
    if (isServerNotebook(open)) _serverBridgeFor(open)?.start();
  }

  /// Close server notebook [nb]'s connection and forget its bridge, for a
  /// notebook that is leaving this device's list (binned, discarded or purged).
  /// Left running, the bridge kept a socket open and went on writing what
  /// arrived into the folder of a notebook no longer shown. A notebook brought
  /// back from the bin makes a new bridge the first time it is asked for.
  Future<void> _dropServerBridge(String nb) async {
    final bridge = _serverBridges.remove(nb);
    if (bridge != null) await bridge.stop();
  }

  /// Where server notebook [nb]'s connection stands, or null for a notebook
  /// that is not on a server.
  ServerLinkState? serverLinkState(String nb) =>
      isServerNotebook(nb) ? _serverBridgeFor(nb)?.linkState : null;

  /// Whether server notebook [nb] was closed with changes the server does
  /// not hold yet (so its dot must not say synced).
  bool serverUnsent(String nb) =>
      isServerNotebook(nb) && (_serverBridgeFor(nb)?.unsentAtStop ?? false);

  /// The page of server notebook [nb] with a file the server would not take
  /// (too big for it, or for the room left), or null. Everything else still
  /// syncs. Null too once no page here uses the file.
  String? serverHeldFilePage(String nb) {
    if (!isServerNotebook(nb)) return null;
    final held = _serverBridgeFor(nb)?.heldFiles ?? const <String>{};
    if (held.isEmpty) return null;
    // Asked for every row of the sidebar at every paint.
    final kept = _heldPageCache[nb];
    if (kept != null && nowMs() - kept.at < 5000) return kept.page;
    final page = _repo.pageUsingBlob(nb, held)?.title;
    _heldPageCache[nb] = (at: nowMs(), page: page);
    return page;
  }

  /// Whether a page of [nb], in the recycle bin or not, uses a file that is
  /// only on this device: the notebook may not leave it then.
  bool _holdsOnlyCopy(String nb) {
    final held = _serverBridgeFor(nb)?.heldFiles ?? const <String>{};
    return held.isNotEmpty &&
        _repo.pageUsingBlob(nb, held, orInBin: true) != null;
  }

  /// Why sending (or the connection) stopped for server notebook [nb].
  ServerProblemKind? serverProblem(String nb) =>
      isServerNotebook(nb) ? _serverBridgeFor(nb)?.problem : null;

  /// Ask to join a server. Returns the account (pending or approved) or
  /// throws [ServerProblem], whose code the screen puts in its own words.
  Future<ServerAccount> joinServer(
      {required String address,
      required String? code,
      String? token,
      String? passcode,
      required String name,
      String? memberId,
      String? email,
      String? org,
      String? orgKey,
      Map<String, dynamic>? waitingFor}) async {
    final a = await ServerAccount.join(
        workspace: _repo.workspaceDir.path,
        address: address,
        code: code,
        token: token,
        passcode: passcode,
        name: name,
        memberId: memberId,
        email: email,
        waitingFor: waitingFor,
        onlyOrg: org,
        orgKey: orgKey,
        label: thisComputerName,
        device: localDeviceId());
    _serverAccounts[a.org] = a;
    return a;
  }

  /// The person's own devices: the list, adding one, and what they ask each
  /// other (docs/server/28).
  OwnDevicesState get ownDevices =>
      _ownDevices ??= OwnDevicesState(this, _repo.workspaceDir.path)
        ..addListener(_changed);

  /// **Sign in with Google or Microsoft** on the server at [address]: starts
  /// it for this device. The caller opens [ServerSignIn.url], asks
  /// [ServerSignIn.poll], and joins with the code it gets.
  Future<ServerSignIn> beginServerSignIn(String address) =>
      ServerAccount.beginSignIn(
          address: address, device: localDeviceId(), label: thisComputerName);

  /// **Sign in with Microsoft** on the server at [address] with no setup by
  /// its owner: the browser part and the server's answer, which is a one-use
  /// code to join with (see [ServerAccount.signInWithAccount]).
  Future<({String state, String? code, String? as, String? reason})>
      signInToServerWithAccount(String address,
              {String provider = 'microsoft',
              void Function(String url)? onPrompt}) =>
          ServerAccount.signInWithAccount(
              address: address,
              provider: provider,
              device: localDeviceId(),
              label: thisComputerName,
              onPrompt: onPrompt);

  /// **Wait for a join request to be answered**, then bring the notebooks in.
  /// One wait per server however often it is asked (the dialog and the app
  /// both listen to the same one). Keeps asking while the app is open; a
  /// failure to reach the server is waited out, never taken as an answer.
  Future<JoinState> watchServerJoin(ServerAccount a) =>
      _serverJoinWatches[a.org] ??= () async {
        try {
          var wait = 0;
          var answer = a.state;
          while (!_disposed && a.waiting) {
            try {
              answer = await a.waitForAnswer();
              wait = 0;
            } on ServerProblem catch (e) {
              if (e.code == 'no_key') return answer;
              await Future<void>.delayed(
                  reconnectWait(++wait, retryAfter: e.retryAfter)); // sleep-ok: the server is away
            }
          }
          if (!_disposed &&
              a.state == JoinState.approved &&
              answer == JoinState.approved) {
            try {
              await addServerNotebooks(a, joined: true);
            } on ServerProblem catch (e) {
              // Tried again the next time the app starts.
              debugPrint('[openote/server] bringing notebooks in: ${e.code}');
            }
            if (!_disposed) _changed();
          }
          return answer;
        } finally {
          _serverJoinWatches.remove(a.org);
        }
      }();

  /// Requests asked before the app last closed are waited on again.
  void _resumeServerJoins() {
    ownDevices.poke();
    for (final a in serverAccounts()) {
      if (a.waiting) unawaited(watchServerJoin(a));
      // Classes and notebooks made since the app last ran, and classes that
      // ended, so the sidebar's headings are up to date (docs/server/19).
      if (a.state == JoinState.approved) {
        unawaited(() async {
          try {
            await addServerNotebooks(a);
          } catch (e) {
            debugPrint('[openote/server] class refresh: $e');
          }
        }());
      }
    }
  }

  /// How the connection to [account] stands, for the Servers list: that of
  /// the open notebook, when it is on that server; null when none of its
  /// notebooks is open (only the open notebook keeps a connection,
  /// docs/server/06 §4).
  ServerLinkState? serverAccountLinkState(ServerAccount account) {
    final open = notebookId;
    if (open == null) return null;
    final raw = _repo.getSetting(AppState._serverKey(open));
    if (raw is! Map || raw['org'] != account.org) return null;
    return serverLinkState(open);
  }

  /// The organisation server notebook [nb] is on, or null.
  String? serverOrgName(String nb) {
    final raw = _repo.getSetting(AppState._serverKey(nb));
    if (raw is! Map || raw['org'] is! String) return null;
    return _serverAccount(raw['org'] as String)?.orgName;
  }

  /// The account notebook [nb]'s server belongs to, or null.
  ServerAccount? serverAccountOf(String nb) {
    final raw = _repo.getSetting(AppState._serverKey(nb));
    if (raw is! Map || raw['org'] is! String) return null;
    return _serverAccount(raw['org'] as String);
  }

  /// Where server notebook [nb] sits in a class, or null when it is not in
  /// one (or not on a server). Read from its own `server.json`, which the
  /// bridge keeps, and kept until the next sync change.
  ClassNotebookInfo? classInfoOf(String nb) {
    if (debugClassInfo != null) return debugClassInfo!(nb);
    return _classInfoRead(nb);
  }

  ClassNotebookInfo? _classInfoRead(String nb) => _classInfo.putIfAbsent(nb, () {
        final raw = _repo.getSetting(AppState._serverKey(nb));
        if (raw is! Map || raw['space'] is! String || raw['org'] is! String) {
          return null;
        }
        final dir = notebookLogDir(nb);
        final st = dir == null ? null : ServerNotebookState.load(dir);
        return ClassNotebookInfo(
          spaceKey: '${raw['org']}/${raw['space']}',
          kind: st?.kind,
          level: st?.level ?? 'read',
          ended: raw['ended'] == true || st?.state == 'archived',
        );
      });

  /// The class [key] (`<org>/<space>`) as this device last heard of it. A
  /// class no longer in the server's list still has a name here, from the
  /// `spacesSeen` setting, and is marked ended.
  ClassSpace? classSpace(String key) {
    if (debugClassSpace != null) return debugClassSpace!(key);
    final slash = key.indexOf('/');
    if (slash < 0) return null;
    final org = key.substring(0, slash), id = key.substring(slash + 1);
    final a = _serverAccount(org);
    final live = a?.spaces.where((s) => s['id'] == id).firstOrNull;
    final seen = (_repo.getSetting(AppState._spacesSeenKey) as Map?)?[key];
    final s = live ?? (seen is Map ? seen : null);
    if (s == null || s['name'] is! String) return null;
    return ClassSpace(
      key: key,
      name: s['name'] as String,
      color: s['color'] as String?,
      lead: s['role'] == 'lead',
      ended: live == null,
    );
  }

  /// The notebooks column sorted into the person's own and each class.
  SidebarLayout get sidebarLayout => layoutSidebar(shownNotebooks,
      infoOf: classInfoOf, spaceOf: classSpace);

  /// Classes this device asked to join and is still waiting on: the title
  /// and who decides, for the sidebar's waiting line.
  List<({String title, String? approver})> get waitingClasses => [
        for (final a in serverAccounts())
          if (a.waiting && a.waitingFor?['title'] is String)
            (
              title: a.waitingFor!['title'] as String,
              approver: a.waitingFor!['approver'] as String?
            )
      ];

  bool isClassFolded(String key) =>
      ((_repo.getSetting(AppState._classFoldKey) as List?) ?? const []).contains(key);

  void setClassFolded(String key, bool folded) {
    final list = [
      ...((_repo.getSetting(AppState._classFoldKey) as List?) ?? const [])
          .whereType<String>()
          .where((k) => k != key),
      if (folded) key,
    ];
    _repo.setSetting(AppState._classFoldKey, list.isEmpty ? null : list);
    navRevision++;
    _changed();
  }

  /// Fold every notebook in [block], and the class with them.
  void foldClass(ClassBlock block) {
    for (final n in [...block.notebooks, ...block.students, ...block.groups]) {
      if (isNotebookUnfolded(n.id)) setNotebookUnfolded(n.id, false);
    }
  }

  /// Hide all of [block]'s notebooks from the sidebar (Manage shows them).
  void hideClass(ClassBlock block) {
    for (final n in [...block.notebooks, ...block.students, ...block.groups]) {
      if (n.id != notebookId) setNotebookHidden(n.id, true);
    }
  }

  /// The class block the open notebook is a person's work in, for the
  /// teacher's next-person strip; null otherwise.
  ClassBlock? get openStudentClass {
    final nb = notebookId;
    if (nb == null) return null;
    final info = classInfoOf(nb);
    if (info == null || info.kind != 'part') return null;
    for (final b in sidebarLayout.classes) {
      if (b.students.any((n) => n.id == nb)) return b;
    }
    return null;
  }

  /// Open [person]'s work at the page with the same title as the one open
  /// now, or at their first page (docs/server/19 §3).
  Future<void> openStudentAtSamePage(NotebookRef student) async {
    final open = pageId == null ? null : node(pageId!);
    final title = open?.title.trim().toLowerCase();
    await selectNotebook(student.id);
    setNotebookUnfolded(student.id, true);
    if (title == null || title.isEmpty) return;
    final match = nodes
        .where((n) =>
            n.kind == NodeKind.page && n.title.trim().toLowerCase() == title)
        .firstOrNull;
    if (match != null) await selectPage(match.id);
  }

  /// The notebooks column widens once, the first time a class appears, when
  /// the person has never set its width themselves (docs/server/19 §1).
  void _widenForClasses() {
    if (_repo.getSetting('navSectionsW') != null) return;
    if (navSectionsW >= kClassColumnWidth) return;
    navSectionsW = kClassColumnWidth;
    _repo.setSetting('navSectionsW', navSectionsW);
  }

  /// Keep [session]'s classes, and mark this server's class notebooks that are
  /// no longer listed as ended. Nothing on the device is removed (owner,
  /// 5 December): an ended class stays, read-only, until the person leaves.
  void _keepClasses(ServerAccount account, ServerSession session) {
    account.keepSpaces(session.spaces);
    _collectHandoutsSoon();
    final seen = Map<String, dynamic>.from(
        (_repo.getSetting(AppState._spacesSeenKey) as Map?) ?? const {});
    for (final s in session.spaces) {
      if (s['id'] is String) seen['${account.org}/${s['id']}'] = s;
    }
    _repo.setSetting(AppState._spacesSeenKey, seen);
    final listed = <String, Map<String, dynamic>>{
      for (final n in session.notebooks)
        if (n['id'] is String) n['id'] as String: n
    };
    for (final n in [..._repo.notebooks]) {
      final raw = _repo.getSetting(AppState._serverKey(n.id));
      if (raw is! Map || raw['org'] != account.org) continue;
      final serverId = raw['notebook'];
      final now = listed[serverId];
      final next = Map<String, dynamic>.from(raw);
      if (now != null) {
        if (now['space'] is String) next['space'] = now['space'];
        next.remove('ended');
      } else if (next['space'] is String) {
        next['ended'] = true;
      }
      if (next.toString() != raw.toString()) {
        _repo.setSetting(AppState._serverKey(n.id), next);
      }
    }
    if (session.spaces.isNotEmpty) _widenForClasses();
    _classInfo.clear();
    navRevision++;
  }

  /// Takes in what [session] says about this server's teams, so notebooks of a team made just now (or on
  /// another device) are grouped under its name. Every place that asks the server for the session calls this,
  /// not only the full "bring in my notebooks" pass, so a team never sits in the sidebar as plain notebooks.
  void rememberClasses(ServerAccount account, ServerSession session) {
    _keepClasses(account, session);
    _changed();
  }

  /// **One person on all their devices**: every so often, brings onto this
  /// device the notebooks this person made on another of their devices
  /// ([addServerNotebooks] picks them out). Each server is asked at most
  /// every ten minutes, and a server that cannot be reached is left for next
  /// time.
  Future<void> bringOwnNotebooks() async {
    for (final a in serverAccounts()) {
      if (_disposed || a.state != JoinState.approved) continue;
      final last = _ownSweep[a.org];
      if (last != null &&
          DateTime.now().difference(last) < const Duration(minutes: 10)) {
        continue;
      }
      _ownSweep[a.org] = DateTime.now();
      try {
        await addServerNotebooks(a);
      } on Object catch (e) {
        debugPrint('[openote/server] own notebooks: $e');
      }
    }
  }

  /// The ids, on [account]'s server, of the server notebooks on this device
  /// (the recycle bin's included).
  Set<String> _serverNotebooksHere(ServerAccount account) => <String>{
        for (final n in [..._repo.notebooks, ..._repo.trashedNotebooks])
          if (_repo.getSetting(AppState._serverKey(n.id)) case {'org': final String o, 'notebook': final String id}
              when o == account.org)
            id
      };

  /// The id on its server of server notebook [nb] here, or null.
  String? serverNotebookId(String nb) => switch (_repo.getSetting(AppState._serverKey(nb))) {
        {'notebook': final String id} => id,
        _ => null,
      };

  /// Whether server notebook [serverId] is on this device.
  bool hasServerNotebook(ServerAccount account, String serverId) =>
      _serverNotebooksHere(account).contains(serverId);

  /// The folder server notebook [id] had here before Remove from this device,
  /// when it is not the account's own (a notebook that was moved to the
  /// server keeps the folder it had). It must be found again: this device's
  /// own log is in it, and without that log the server would hold more of it
  /// than this device does, which stops all sending.
  String? _keptServerFolder(String id) {
    final dir = _repo.getSetting('${AppState._serverFolderKey}$id');
    if (dir is! String || !Directory(dir).existsSync()) return null;
    return ServerNotebookState.load(dir).notebook == id ? dir : null;
  }

  Future<bool> _addServerNotebook(ServerAccount account, Map<String, dynamic> n,
      {void Function(String title)? onNotebook}) async {
    final id = n['id'] as String;
    final title = (n['title'] is String && (n['title'] as String).trim().isNotEmpty)
        ? (n['title'] as String).trim()
        : strings.defaultNotebookName;
    onNotebook?.call(title);
    final String dir;
    try {
      dir = _keptServerFolder(id) ?? account.notebookDir(id);
    } on ServerProblem {
      return false;
    }
    OpLogStore(Directory(dir))
        .ensureInitialised(notebookId: id, title: title, words: strings);
    final st = ServerNotebookState.load(dir)
      ..notebook = id
      ..title = title
      ..kind = n['kind'] as String?
      ..level = n['level'] as String? ?? 'read'
      ..state = n['state'] as String? ?? 'active';
    st.save();
    final ref = await _repo.adoptLogDirectory(dir, title: title);
    _repo.setSetting(AppState._serverKey(ref.id), {
      'org': account.org,
      'notebook': id,
      if (n['space'] is String) 'space': n['space'],
    });
    // Feedback and Drafts notebooks are worked in from the marking panel, never opened from the sidebar.
    if (n['purpose'] is String) {
      _repo.setSetting('${AppState._purposeKey}${ref.id}', n['purpose']);
    }
    // **Read in all the way before it is listed or opened**, for the reason
    // joinNotebookFromFolder gives: a page opened half-folded is an old page.
    final bridge = _serverBridgeFor(ref.id);
    if (bridge != null) {
      bridge.start();
      await bridge.caughtUp(timeout: const Duration(seconds: 60));
      await _syncPullComplete(ref.id);
      if (notebookId != ref.id) unawaited(bridge.stop());
    }
    return true;
  }

  /// The servers a notebook can be moved to (docs/server/14 §3.4): every one
  /// this device has joined where this person may add notebooks (the owner,
  /// or anyone once the owner allows it). Personal servers come first, then
  /// the rest, each by name, so a person with several servers chooses where
  /// it goes. A server that does not take personal notebooks refuses, and the
  /// move says so.
  List<ServerAccount> moveTargets() {
    final all = [
      for (final a in serverAccounts())
        if (a.state == JoinState.approved && a.mayAddNotebooks) a
    ];
    all.sort((x, y) {
      final p = (x.kind == 'personal' ? 0 : 1) - (y.kind == 'personal' ? 0 : 1);
      return p != 0
          ? p
          : x.orgName.toLowerCase().compareTo(y.orgName.toLowerCase());
    });
    return all;
  }

  /// Whether notebook [nb] can be moved to a server: one kept on this device,
  /// or one in a cloud folder, which then leaves that folder on this device
  /// ([moveNotebookToServer]). A Drive folder notebook or one that syncs
  /// through git is not offered it (14 §3.4).
  bool canMoveToServer(String nb) {
    if (isServerNotebook(nb) || isFolderNotebook(nb)) return false;
    final git = _repo.getSetting(_gitKey(nb));
    if (git is Map && git['enabled'] == true) return false;
    return notebookLogDir(nb) != null;
  }

  /// The cloud folder notebook [nb] syncs through, by name, when moving it to
  /// a server would take it out of one: what the move's question names.
  String? moveToServerLeaves(String nb) {
    final dir = notebookLogDir(nb);
    if (dir == null) return null;
    return cloudFolderContaining(dir, also: _syncRoots)?.name;
  }

  /// **Forget server [account] on this device** (docs/server/15 B1). This
  /// device signs itself out on the server when it can reach it; each of the
  /// server's notebooks becomes an ordinary notebook in the folder it is in
  /// now; then the account file is moved aside and the key dropped. Nothing
  /// in any notebook is deleted. Returns how many notebooks it kept.
  Future<int> forgetServer(ServerAccount account) async {
    var signedOut = account.state != JoinState.approved;
    if (account.state == JoinState.approved) {
      try {
        await account
            .manage('DELETE', '/api/v1/me/devices/${account.device}')
            .timeout(const Duration(seconds: 10));
        signedOut = true;
      } catch (e) {
        // Away, or another organisation now: the server's admin can still
        // remove this device. Forgetting here goes ahead either way.
        debugPrint('[openote/server] signing out of ${account.org}: $e');
      }
    }
    var kept = 0;
    for (final n in [..._repo.notebooks, ..._repo.trashedNotebooks]) {
      final raw = _repo.getSetting(AppState._serverKey(n.id));
      if (raw is! Map || raw['org'] != account.org) continue;
      final bridge = _serverBridges.remove(n.id);
      if (bridge != null) await bridge.stop();
      _repo.setSetting(AppState._serverKey(n.id), null);
      kept++;
    }
    // Not signed out: the key stays, so joining this server again can sign
    // this device out first and then join as new.
    account.forget(keepKey: !signedOut);
    _serverAccounts.remove(account.org);
    _serverJoinWatches.remove(account.org);
    _invalidateSyncStatus();
    _changed();
    return kept;
  }

  /// The account already joined at [address], if any: for "this address now
  /// belongs to another organisation", where the old one can be forgotten.
  ServerAccount? serverAccountAt(String address) {
    final origin = serverOrigin(address);
    if (origin == null) return null;
    return serverAccounts().where((a) => a.origin == origin).firstOrNull;
  }

  /// The sharing of server notebook [nb], when this person may share it: its
  /// owner, on a personal server (docs/server/14 §3.2). Null otherwise.
  NotebookSharing? sharingFor(String nb) {
    final raw = _repo.getSetting(AppState._serverKey(nb));
    if (raw is! Map) return null;
    final org = raw['org'], notebook = raw['notebook'];
    if (org is! String || notebook is! String) return null;
    final account = _serverAccount(org);
    if (account == null) return null;
    // On an organisation's server, a notebook of someone's own and not a
    // team's, by whoever a role lets share.
    if (account.kind != 'personal' &&
        (raw['space'] is String ||
            !account.hasRoles ||
            !account.may('notebooks.share'))) {
      return null;
    }
    final dir = notebookLogDir(nb);
    if (dir == null || ServerNotebookState.load(dir).level != 'manage') {
      return null;
    }
    return NotebookSharing(account, notebook);
  }

  /// **Move notebook [nb] to [account]'s server** (docs/server/14 §3.4): a
  /// new notebook there, filled from this one, which then syncs through it.
  /// The notebook keeps its folder, its pages and its history on this device,
  /// and nothing is read back.
  ///
  /// Returns null when it moved, or the [ServerProblem] code. On any failure
  /// the notebook here is as it was, and the half-made one on the server goes
  /// to its bin.
  Future<String?> moveNotebookToServer(String nb, ServerAccount account,
      {void Function(int done, int all)? onProgress}) async {
    if (!canMoveToServer(nb)) return 'forbidden';
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    final dir = notebookLogDir(nb);
    if (ref == null || dir == null) return 'not_found';
    // Everything typed so far is in the log before the log is read.
    await flushSave();
    final id = newId();
    var made = false;
    try {
      await account.manage('POST', '/api/v1/notebooks',
          body: {'id': id, 'title': ref.title, 'kind': 'personal'});
      made = true;
      final result = await ServerImport(
        link: ImportAccountLink(account),
        notebook: id,
        store: OpLogStore(Directory(dir)),
        self: account.device,
      ).run(onProgress: onProgress);
      // **Out of a cloud folder, on this device only** (owner, 18 December
      // 2026: "Still allow it, but have a confirmation popup and say they
      // will need to manually share access again"). The notebook's folder is
      // copied beside the server's other notebooks and this device follows
      // the copy; the one in the cloud folder is left exactly as it was, for
      // whoever else uses it there. Two ways of syncing one folder at once
      // would have the cloud client and the server both writing the same
      // logs. A failed copy changes nothing here (the registry moves only
      // after every byte is checked) and lands in the catch below.
      var into = dir;
      if (cloudFolderContaining(dir, also: _syncRoots) != null) {
        into = await _relocateLog(nb, () => _repo.moveNotebookTo(nb, '',
            exactDir: account.notebookDir(id), keepSource: true));
        _invalidateSyncStatus();
        if (nb == notebookId) {
          await _loadNotebook();
          unawaited(_startWatching());
        }
      }
      // Only now does the folder know about the server: the next connection
      // finds it holds everything up to [lastPos] and reads nothing again.
      ServerNotebookState.load(into)
        ..notebook = id
        ..epoch = result.epoch
        ..have = result.lastPos
        ..sent = result.sent
        ..title = ref.title
        ..held = result.held
        ..kind = 'personal'
        ..level = 'manage'
        ..state = 'active'
        ..save();
      _repo.setSetting(AppState._serverKey(nb), {'org': account.org, 'notebook': id});
    } catch (e) {
      // Anything at all: the folder is untouched, so the notebook is as it
      // was, and the half-made copy goes to the server's bin.
      if (e is! ServerProblem) debugPrint('[openote/server] move: $e');
      if (made) {
        try {
          await account.manage('DELETE', '/api/v1/notebooks/$id');
        } on ServerProblem catch (e2) {
          debugPrint('[openote/server] could not bin the half-moved notebook: ${e2.code}');
        }
      }
      return e is ServerProblem ? e.code : 'failed';
    }
    _invalidateSyncStatus();
    if (notebookId == nb) _followServerNotebook(nb);
    _changed();
    await _dropUntouchedStarter(account, nb);
    return null;
  }

  // ---- The starter notebook of a new server --------------------------------
  //
  // Every new server gets one notebook of its own, in the person's list, so
  // there is somewhere to write straight away. If the person then moves a
  // notebook they already have onto the server, the starter goes, but only
  // after that move has fully worked and only while nothing has been written
  // in it, here or by anyone else. Anything written keeps it.

  static String _starterKey(String org) => 'starter:$org';

  /// Makes the starter notebook for [account] if it has none. Safe to call
  /// again (a resumed setup, a dropped connection): the one already made is
  /// carried on, never a second, and one the person removed is not made again.
  /// Returns whether a starter is there now. Never throws.
  Future<bool> ensureStarterNotebook(ServerAccount account) async {
    try {
      final key = _starterKey(account.org);
      final saved = _repo.getSetting(key);
      String? nb;
      if (saved is Map) {
        if (saved['dropped'] == true) return false;
        final id = saved['nb'];
        if (id is String && _repo.notebooks.any((n) => n.id == id)) {
          if (saved['server'] is String) return true;
          nb = id; // made here but not yet on the server: carry on
        } else {
          return false; // removed by the person: not made again
        }
      }
      if (nb == null) {
        await flushSave();
        final colour = nextNotebookColour;
        final ref = await _repo.createNotebook(strings.defaultNotebookName);
        setNotebookColour(ref.id, colour);
        nb = ref.id;
        _repo.setSetting(key, {'nb': nb});
      }
      final failed = await moveNotebookToServer(nb, account);
      if (failed != null) return false;
      final dir = notebookLogDir(nb);
      final st = dir == null ? null : ServerNotebookState.load(dir);
      final raw = _repo.getSetting(AppState._serverKey(nb));
      if (st == null || raw is! Map) return false;
      _repo.setSetting(key, {
        'nb': nb,
        'server': raw['notebook'],
        'have': st.have,
        'sent': st.sent,
      });
      _changed();
      return true;
    } catch (e) {
      debugPrint('[openote/server] starter notebook: $e');
      return false;
    }
  }

  /// Whether [account]'s starter notebook has had nothing written in it.
  bool _starterUntouched(String nb, Map saved) {
    final dir = notebookLogDir(nb);
    if (dir == null) return false;
    final st = ServerNotebookState.load(dir);
    return st.have == saved['have'] && st.sent == saved['sent'];
  }

  /// After [except] was moved to [account]'s server: removes the starter
  /// there, when it is still untouched and everything it holds is on the
  /// server. Does nothing otherwise.
  Future<void> _dropUntouchedStarter(
      ServerAccount account, String except) async {
    try {
      final key = _starterKey(account.org);
      final saved = _repo.getSetting(key);
      if (saved is! Map || saved['dropped'] == true) return;
      final nb = saved['nb'], server = saved['server'];
      if (nb is! String || server is! String || nb == except) return;
      if (!_repo.notebooks.any((n) => n.id == nb)) return;
      if (!_starterUntouched(nb, saved)) return;
      // Out of this device's list first (which itself waits until everything
      // is on the server), then into the server's bin. Marked first, so a
      // failure part way never makes a second starter.
      _repo.setSetting(key, {'dropped': true});
      if (!await deleteNotebook(nb)) {
        _repo.setSetting(key, saved);
        return;
      }
      try {
        await account.manage('DELETE', '/api/v1/notebooks/$server');
      } on ServerProblem catch (e) {
        debugPrint('[openote/server] could not bin the starter: ${e.code}');
      }
    } catch (e) {
      debugPrint('[openote/server] starter notebook: $e');
    }
  }

  /// Join a notebook from a git URL — the other half of publishing one.
  ///
  /// "I want to be able to create and push my notebook to github from within
  /// the app" has a second machine at the end of it, and this is that machine.
  /// Paste the URL, get the notebook.
  ///
  /// Returns null on success, or a message to show. Never throws.
  ///
  /// The order is: clone, register, select, turn git on, pull. Selecting
  /// BEFORE writing the git setting matters — [setGitEnabled] keys on
  /// `notebookId` and `_git` resolves `currentNotebook.logDirPath`, so doing
  /// it earlier would file the new notebook's remote under the old notebook's
  /// name and point the sync at the wrong directory.
  Future<String?> joinNotebookFromGit(String url,
      {void Function(String stage)? onProgress}) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return strings.joinGitPasteAddress;
    if (await GitSync.gitExecutable() == null) {
      return strings.syncGitMissing;
    }

    // Already here? Match on the remote recorded for each notebook, INCLUDING
    // ones whose git switch is currently off — turning it off keeps the
    // address on disk, so reading through `gitRemoteFor` would miss a notebook
    // the user had merely paused and clone a second ~100 MB copy beside it.
    for (final n in [..._repo.notebooks, ..._repo.trashedNotebooks]) {
      final raw = _repo.getSetting(_gitKey(n.id));
      final known = raw is Map ? raw['remote'] : null;
      if (known is String && AppState._sameRepo(known, trimmed)) {
        await selectNotebook(n.id);
        return null;
      }
    }

    onProgress?.call(strings.joinGitDownloading);
    // Named from the URL rather than the manifest, because the directory has
    // to exist before the manifest inside it can be read.
    final name = repoNameFor(AppState._repoNameFromUrl(trimmed));
    final into = _repo.freeLogDirPath(name);
    final cloned =
        await GitSync.clone(trimmed, into, token: _githubToken);
    if (!cloned.ok) {
      try {
        final d = Directory(into);
        if (d.existsSync()) d.deleteSync(recursive: true);
      } catch (_) {
        // A half-clone left behind would make the next attempt fail with
        // "there is already something there", which reads as a different
        // problem than the one that actually happened.
      }
      return _explainClone(cloned.message);
    }

    // The manifest is the notebook's own name for itself, and it is better
    // than the repository's: someone's "Year 12 — Physics" became
    // "Year-12-Physics" on the way to GitHub, and this puts it back.
    var title = name;
    String? knownId;
    try {
      final mf = File(p.join(into, 'manifest.json'));
      if (mf.existsSync()) {
        final j = jsonDecode(mf.readAsStringSync());
        if (j is Map) {
          final t = j['title'];
          if (t is String && t.trim().isNotEmpty) title = t.trim();
          final i = j['notebookId'];
          if (i is String && i.isNotEmpty) knownId = i;
        }
      }
    } catch (_) {
      // A missing or unreadable manifest is not fatal — the logs are the
      // notebook, and the name is cosmetic.
    }
    if (knownId == null) {
      // Not an Openote notebook, or one from before manifests. Either way the
      // pull below would produce an empty notebook and no explanation.
      if (!Directory(p.join(into, 'ops')).existsSync()) {
        try {
          Directory(into).deleteSync(recursive: true);
        } catch (_) {}
        return strings.joinGitNotNotebook;
      }
    }

    onProgress?.call(strings.navOpening);
    final ref = await _repo.adoptLogDirectory(into, title: title);
    await selectNotebook(ref.id);
    // Git on, with the address it came from, so it keeps in step from here
    // without the user setting anything up. `setGitEnabled` runs a cycle,
    // which is the pull that materialises the notebook into its empty
    // container.
    await setGitEnabled(true, remote: trimmed);
    onProgress?.call(strings.openFolderReading);
    // Explicitly as well, because `setGitEnabled`'s cycle only folds what
    // `syncOnce` returns from and a fresh clone's ops are already on disk
    // before the first pull ever runs.
    await syncPull(ref.id);
    reloadNodes();
    await _loadNotebook();
    _changed();
    return null;
  }

  /// Git's clone failures, in words that say what to do.
  String _explainClone(String message) {
    final m = message.toLowerCase();
    if (m.contains('authentication failed') ||
        m.contains('could not read username') ||
        m.contains('terminal prompts disabled')) {
      return strings.joinGitNeedsSignIn;
    }
    if (m.contains('repository not found') || m.contains('not found')) {
      return strings.joinGitNotFound;
    }
    if (m.contains('could not resolve host')) return strings.joinGitUnreachable;
    return strings.joinGitFetchFailed(message.split('\n').first);
  }

  /// Create a repository on GitHub for this notebook, and push it there.
  ///
  /// The whole point of the feature: one button, from an empty notebook to
  /// notes that exist somewhere other than this laptop. Returns null on
  /// success, or a message.
  ///
  /// Order matters. The repository is created FIRST and the remote set only
  /// once GitHub has confirmed it, because a remote pointing at a repository
  /// that does not exist is a notebook that reports a sync failure every
  /// minute forever.
  Future<String?> createGitHubRepo({bool private = true, String? name}) async {
    if (!githubConnected) return strings.gitConnectFirst;
    if (notebookId == null) return strings.gitOpenFirst;
    if (gitBusy) return null;
    gitBusy = true;
    _gitSay(strings.gitCreating);
    _changed();
    try {
      final made = await GitHubApi(_githubToken!,
              baseUrl: AppState.debugGitHubBase, words: strings)
          .createRepo(
          name?.trim().isNotEmpty == true
              ? repoNameFor(name!)
              : repoNameFor(currentNotebook.title),
          private: private,
          description: strings.gitRepoDescription(currentNotebook.title));
      if (!made.ok) {
        _gitSay(made.error, failed: true);
        return made.error;
      }
      _gitEnabled = true;
      _gitRemote = made.cloneUrl;
      _repo.setSetting(
          _gitKey(notebookId!), {'enabled': true, 'remote': _gitRemote});
      final git = _git;
      await git.init();
      await git.setRemote(_gitRemote!);
      // The notebook is shared as of this line. Copy the blob bytes out before
      // the push, or the repository gets op logs referencing pictures it does
      // not contain.
      materialiseBlobsIfShared(notebookId!);
      _invalidateSyncStatus();
      _gitSay(strings.gitSending(made.fullName!));
      _changed();
      await flushSave();
      // stays-english: a commit message
      final pushed = await git.syncOnce(message: 'Openote: ${currentNotebook.title}');
      if (!pushed.ok) {
        // The repository is real and the remote is set, so this is recoverable
        // by pressing Sync now — say so rather than leaving them wondering
        // whether to create another one.
        _gitSay(
            strings.gitCreatedNotSent(
                made.fullName!, pushed.message.split('\n').first),
            failed: true);
        return gitStatus;
      }
      _gitSay(strings.gitSent(made.fullName!));
      return null;
    } catch (e) {
      _gitSay(strings.gitCreateFailed('$e'), failed: true);
      return gitStatus;
    } finally {
      gitBusy = false;
      _changed();
    }
  }

  /// Run one cycle now, and report what happened.
  ///
  /// Never throws: a sync failure is a message, not an exception. It is also
  /// never silent — a push that did not happen while the user believes their
  /// notes are safe elsewhere is the one outcome worth being loud about.
  /// Returns how many of the other devices' changes this cycle brought in, so
  /// a caller that asked for it by hand can say what happened.
  Future<int> syncGitNow() async {
    if (!_gitEnabled || notebookId == null || gitBusy) return 0;
    final nb = notebookId!;
    var folded = 0;
    gitBusy = true;
    _changed();
    try {
      // The logs have to be on disk before they can be committed.
      await flushSave();
      // stays-english: a commit message
      final r = await _git.syncOnce(message: 'Openote: ${currentNotebook.title}');
      // **Fold in whatever the pull brought down.** Without this the cycle was
      // only half a sync: `git pull` wrote the other device's log files into
      // `ops/` and then nothing read them, so the notes arrived on disk and
      // stayed invisible. Worse than invisible — the recorder replays them at
      // the next launch WITHOUT writing them to the container, and the next
      // local save is diffed against that state, so an edit here can undo an
      // edit there.
      //
      // Unconditional, deliberately. `syncOnce` is pull → commit → push, and a
      // failure at the commit or the push says nothing about the pull that
      // already succeeded: those files are on disk either way, and refusing to
      // read them because a later step failed is how a merge gets lost.
      // `syncPull` is cheap when there is nothing pending — it reads the
      // watermark and returns 0.
      folded = await syncPull(nb);
      githubRejected =
          !r.ok && githubConnected && isGitSignInFailure(r.message);
      _gitSay(
          r.ok
              ? (folded > 0
                  ? strings.shellPulled(folded)
                  : strings.shellAlreadyUpToDate)
              : strings.gitSyncFailed(friendlyGitFailure(r.message,
                  connected: githubConnected, words: strings)),
          failed: !r.ok);
    } catch (e) {
      _gitSay(strings.gitSyncFailed('$e'), failed: true);
    } finally {
      gitBusy = false;
      _invalidateSyncStatus();
      _changed();
    }
    return folded;
  }

  /// Ask for a sync once the user stops typing.
  ///
  /// Long — a minute — and deliberately so. Saving is debounced at 700ms
  /// because losing edits matters; a commit every 700ms would be a commit per
  /// sentence and a push per commit, which is noise on the remote and a
  /// network round trip while someone is mid-paragraph. A minute of quiet is
  /// a natural pause, and shutdown flushes anything still pending.
  void scheduleGitSync() {
    if (!_gitEnabled) return;
    _gitDebounce?.cancel();
    _gitDebounce = Timer(const Duration(seconds: 60), syncGitNow);
  }
}
