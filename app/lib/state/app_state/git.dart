// Syncing a notebook with git, and the GitHub account that makes it easy.
// What it remembers is declared in app_state.dart, like every field here.
part of '../app_state.dart';

extension AppGit on AppState {
  // ── Git as a sync transport (PLANNING: "git/github integration") ──────
  //
  // The engine is sync/git_sync.dart; this is the part that decides WHEN.

  String _gitKey(String nb) => 'git:$nb';

  /// Is this notebook backed by a git remote?
  bool get gitEnabled => _gitEnabled;

  String? get gitRemote => _gitRemote;

  /// **The SSH private key this notebook authenticates with**, or null for
  /// whatever the machine's agent and `~/.ssh/config` already offer.
  ///
  /// Per notebook, like the remote and unlike the GitHub account, because that
  /// is the shape of the need it answers (issue #10): *"if you have a separate
  /// git user (eg on self hosted Forgejo) for your notes"*. The notes go to one
  /// server as one identity while everything else on the machine keeps using
  /// the default key.
  String? get gitSshKey => _gitSshKey;

  void _gitSay(String? words, {bool failed = false}) {
    gitStatus = words;
    gitFailed = failed;
  }

  Future<void> checkGitAvailable() async {
    gitAvailable = await GitSync.gitExecutable() != null;
    _changed();
  }

  /// Re-read this notebook's git settings.
  ///
  /// Called from EVERY notebook-open path, and there are two — `_loadNotebook`
  /// and `init`, which opens the last notebook inline rather than through it.
  /// Wiring only one is precisely how the passcode gate came to evaporate on
  /// restart in 0.4.2; the same trap was waiting here.
  void reloadGit() {
    // The account is global and the remote is per notebook, but they are
    // reloaded together so there is only ONE thing every open path has to
    // remember to call. Two reload methods and two call sites is four chances
    // to wire three of them, which is the shape the passcode bug had.
    reloadGitHub();
    _gitEnabled = false;
    _gitRemote = null;
    _gitSshKey = null;
    githubRejected = false;
    _gitSay(null);
    _gitDebounce?.cancel();
    if (notebookId == null) return;
    final raw = _repo.getSetting(_gitKey(notebookId!));
    if (raw is! Map) return;
    _gitEnabled = raw['enabled'] == true;
    _gitRemote = raw['remote'] as String?;
    _gitSshKey = raw['sshKey'] as String?;
  }

  Future<void> setGitEnabled(bool on, {String? remote}) async {
    if (notebookId == null) return;
    _gitEnabled = on;
    if (remote != null) _gitRemote = remote.trim().isEmpty ? null : remote.trim();
    _persistGitSettings();
    if (on) {
      final git = _git;
      await git.init();
      if (_gitRemote != null) await git.setRemote(_gitRemote!);
      // Before the first sync, not after: the cycle commits whatever is in the
      // directory, and a notebook that has just become shared has all of its
      // blob bytes still inside the container. Pushing first would send op logs
      // referencing pictures that are not there.
      materialiseBlobsIfShared(notebookId!);
      await syncGitNow();
    }
    // The dot, the chip and the storage figures all read a status memoised for
    // five seconds; without this they keep saying "this computer only" for a
    // moment after the user has just watched a push succeed.
    _invalidateSyncStatus();
    _changed();
  }

  /// The connected account's username, or null when none is connected.
  String? get githubLogin => _githubLogin;

  bool get githubConnected => _githubToken != null && _githubToken!.isNotEmpty;

  /// This notebook's working tree, authenticated if an account is connected.
  ///
  /// Every git call goes through here so that connecting an account is enough
  /// to make ordinary background syncs authenticate too — otherwise the
  /// create-and-push button would work and the timer that runs a minute later
  /// would start failing, which is the worst of both.
  GitSync get _git => GitSync(currentNotebook.logDirPath,
      token: _githubToken, sshKey: _gitSshKey);

  /// This notebook's git settings row, or no row at all when there is nothing
  /// left worth remembering.
  ///
  /// One writer, so the remote, the key and the enabled flag can never
  /// disagree about whether the row should exist.
  void _persistGitSettings() {
    _repo.setSetting(
        _gitKey(notebookId!),
        _gitEnabled || _gitRemote != null || _gitSshKey != null
            ? {
                'enabled': _gitEnabled,
                'remote': _gitRemote,
                if (_gitSshKey != null) 'sshKey': _gitSshKey,
              }
            : null);
  }

  /// Point this notebook's git at a particular SSH key, or back at the
  /// machine's default. See [gitSshKey].
  ///
  /// Stored in the notebook's settings and NEVER in `.git/config`: that file
  /// is inside the replicated directory, so a path that is right here is wrong
  /// on every other machine the notebook reaches.
  ///
  /// **Writes the setting and stops.** Routing this through [setGitEnabled] —
  /// which is where it started, to share the writer — meant that choosing a
  /// key silently ran `git init`, rewrote `.gitignore`, made a commit and
  /// pushed. Changing which key you sign in with is not a reason to sync, and
  /// the dialog has a Sync now button an inch away for when it is.
  void setGitSshKey(String? path) {
    if (notebookId == null) return;
    final v = path?.trim();
    _gitSshKey = v == null || v.isEmpty ? null : v;
    _persistGitSettings();
    _changed();
  }

  void reloadGitHub() {
    final raw = _repo.getSetting(AppState._githubKey);
    if (raw is! Map) {
      _githubToken = null;
      _githubLogin = null;
      return;
    }
    _githubLogin = raw['login'] as String?;
    final legacy = raw['token'] as String?;
    if (legacy != null && legacy.isNotEmpty) {
      // A workspace written before 0.8: the token is sitting in
      // `workspace.json` in clear text. Keep it usable right now, and move it
      // where it belongs — the scrub rewrites the file (and its backup)
      // without the token, so this branch runs at most once per workspace.
      _githubToken = legacy;
      debugGitHubScrub = _scrubLegacyGitHubToken(legacy)..ignore();
    } else {
      _githubToken = SecretStore.read(AppState._githubSecret);
      // A login with no key behind it must not read as "signed in" anywhere —
      // `githubConnected` would say false while dialogs showed the name.
      if (_githubToken == null) _githubLogin = null;
    }
  }

  /// Move a clear-text token out of `workspace.json` and into the OS store.
  ///
  /// The order is store-first, scrub-always: even if the store refuses the
  /// token (no store on this machine), the clear-text copy still goes —
  /// leaving it would keep the exact exposure this exists to end. The user is
  /// then signed out at the next start and reconnects, at which point
  /// [connectGitHub] explains what is missing in plain words.
  Future<void> _scrubLegacyGitHubToken(String token) async {
    await SecretStore.write(AppState._githubSecret, token);
    _repo.setSetting(
        AppState._githubKey, {if (_githubLogin != null) 'login': _githubLogin});
    await _repo.flushSettingsScrub();
  }

  /// Check a token and remember it if GitHub accepts it.
  ///
  /// Verified BEFORE it is stored, so "connected" never means "we kept a
  /// string you pasted and will find out it was wrong at the next push".
  /// Returns null on success, or a message to show.
  Future<String?> connectGitHub(String token) async {
    final t = token.trim();
    if (t.isEmpty) return strings.gitPasteToken;
    final login =
        await GitHubApi(t, baseUrl: AppState.debugGitHubBase, words: strings).login();
    if (login == null) return strings.gitTokenRejected;
    // Into the OS password store, never into a file. If this machine has no
    // store to offer, the answer is "not saved", said plainly — a clear-text
    // file is not a fallback (task #73).
    final kept = await SecretStore.write(AppState._githubSecret, t);
    if (!kept) {
      return [
        strings.gitTokenNotSaved,
        if (Platform.isLinux) strings.gitTokenNotSavedLinux,
      ].join(' ');
    }
    _githubToken = t;
    _githubLogin = login;
    // The refusal on screen was about the token just replaced.
    if (githubRejected) _gitSay(null);
    githubRejected = false;
    // Only the LOGIN goes in the workspace file — it is the display name, not
    // a secret. The token's absence here is load-bearing and pinned by test.
    _repo.setSetting(AppState._githubKey, {'login': login});
    _changed();
    return null;
  }

  void disconnectGitHub() {
    _githubToken = null;
    _githubLogin = null;
    githubRejected = false;
    SecretStore.delete(AppState._githubSecret);
    _repo.setSetting(AppState._githubKey, null);
    _changed();
  }

  /// Remove a notebook's leftover `.git` folder when Git sync is off for it
  /// and [GitLeftovers.leftoverVerdict] says nothing would be lost.
  ///
  /// Not while Git sync is on, and not mid-sync. Turning sync back on later
  /// starts a fresh history, which is what turning it on always did.
  Future<int?> _clearGitLeftover(String nb) async {
    try {
      final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
      if (ref == null || gitBusy) return null;
      final raw = _repo.getSetting(_gitKey(nb));
      if (raw is Map && raw['enabled'] == true) return null;
      if (nb == notebookId && _gitEnabled) return null;
      if (!Directory('${ref.logDirPath}/.git').existsSync()) return null;
      final freed = await GitSync(ref.logDirPath).clearLeftover();
      if (freed != null && freed > 0) {
        debugPrint('[openote/git] cleared leftover history for $nb '
            '($freed bytes)');
        _invalidateSyncStatus();
        notifyListeners();
      }
      return freed;
    } catch (_) {
      return null;
    }
  }

  @visibleForTesting
  Future<int?> clearGitLeftoverForTest(String nb) => _clearGitLeftover(nb);
}
