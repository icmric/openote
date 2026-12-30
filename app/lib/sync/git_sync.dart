import 'dart:io';

import 'package:path/path.dart' as p;

import '../l10n/l10n.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

/// Syncing a notebook through a git remote.
///
/// **Why this fits, and what it is allowed to touch.** A notebook is two
/// things on disk: a `.onote` SQLite container and a `.onotebook` directory of
/// per-device op logs, blobs and media. Only the SECOND goes into git, and
/// that is not a preference — ADR-0006 §3 makes the container a local cache
/// that is never synced, because it is a WAL database rewritten on every save.
/// Committing one would put a large opaque binary into every commit, and two
/// machines pulling each other's copy is the corruption case the whole op-log
/// design exists to avoid.
///
/// The logs are the opposite, and this is the part that makes git a genuinely
/// good transport rather than a clever one: they are APPEND-ONLY and there is
/// ONE FILE PER DEVICE. Two machines therefore never write the same file, so a
/// merge is not a merge — both sides simply have files the other lacks. Blobs
/// are content-addressed, so the same is true of them. The conflict case that
/// makes git-as-sync miserable for ordinary documents does not arise.
///
/// **Credentials, and where they are not.** By default nothing here reads or
/// transmits a password: every remote operation runs the user's own `git`,
/// which uses whatever credential helper they already have. That covers people
/// with SSH keys or a working credential manager, and it was the whole story
/// until "no extra steps required outside the app" — creating a repository on
/// GitHub needs a token, and a token that can create a repository can also
/// push, so [token] carries it through to git as well.
///
/// When it is set, it is passed through the ENVIRONMENT to an inline
/// credential helper, never on the command line and never into `.git/config`.
/// Both of the obvious shortcuts leak: a token in the remote URL
/// (`https://<token>@github.com/…`) is written to a config file that gets
/// copied between machines and pasted into bug reports, and a token in an
/// `-c http.extraHeader=…` argument is visible to every other process on the
/// machine for as long as git runs. The environment is neither.
/// Is this an address ssh will be asked to open?
///
/// The two shapes git accepts: `ssh://git@host/path`, and the scp-like
/// `git@host:path` that every server's copy button actually hands out.
///
/// Deliberately loose. It decides whether to OFFER the key control, so
/// guessing wrong costs one extra row on screen — not a broken sync — and the
/// people this matters to are the ones typing the second shape.
bool isSshRemote(String remote) {
  final r = remote.trim();
  if (r.isEmpty) return false;
  if (r.startsWith('ssh://')) return true;
  if (r.startsWith('http://') || r.startsWith('https://')) return false;
  // `user@host:something`. The colon must come AFTER the `@`, or a Windows
  // path handed in as a local remote — `C:/Users/me/notes` — reads as a host.
  final at = r.indexOf('@');
  return at > 0 && r.indexOf(':', at) > at;
}

class GitSync {
  const GitSync(this.dir, {this.token, this.sshKey});

  /// The `.onotebook` directory. The repository root is this directory itself,
  /// so a notebook is a repository and nothing outside it is ever staged.
  final String dir;

  /// A GitHub token to authenticate remote operations with, when the user has
  /// connected an account. Null means "use whatever git is already set up
  /// with", which is the right answer for SSH remotes and for anyone who has
  /// their own credential helper.
  final String? token;

  /// **A specific SSH private key to authenticate with**, or null for
  /// whatever the user's agent and `~/.ssh/config` already offer.
  ///
  /// Issue #10: *"It would be great if it was possible to explicitly use other
  /// ssh keys for git, so for example if you have a separate git user (eg on
  /// self hosted Forgejo) for your notes."* Without it, somebody whose default
  /// key belongs to a different account cannot sync at all — so this is not a
  /// convenience for them, it is whether the feature works.
  final String? sshKey;

  /// The environment variable the helper reads the token out of.
  static const _tokenVar = 'OPENOTE_GIT_TOKEN';

  /// Arguments that point git's ssh at [sshKey], for one invocation.
  ///
  /// **`IdentitiesOnly=yes` is not optional.** Without it `-i` only ADDS a key
  /// to the set ssh offers, and an agent holding several offers its own first;
  /// a server that rejects after too many attempts then gives up before the
  /// right key is ever tried. The symptom is "too many authentication
  /// failures" from a key that is demonstrably correct — which is the
  /// situation the person asking for this is already in.
  ///
  /// **Forward slashes, always.** git hands this value to a shell to split, so
  /// the backslashes in a Windows path are escape characters and the path
  /// arrives mangled. ssh on Windows accepts forward slashes, so the safe form
  /// is also the portable one.
  ///
  /// Quoted, because a path with a space in it is the common case and not the
  /// exotic one: the default Windows home directory is a person's full name.
  ///
  /// Never written into `.git/config`, for the reason the token is not: the
  /// notebook directory is replicated, and a path that is right on this
  /// machine is wrong on every other one.
  List<String> get _sshArgs => sshKey == null || sshKey!.trim().isEmpty
      ? const []
      : [
          '-c',
          'core.sshCommand=ssh -i ${sshKeyArg(sshKey!)} '
              '-o IdentitiesOnly=yes',
        ];

  /// **[sshKey] as ONE shell word, quotes included.** Never wrap the result in
  /// quotes of your own — it is already a complete argument.
  ///
  /// This used to hand back a bare path for the caller to wrap in DOUBLE
  /// quotes, which is wrong, and wrong in the way that matters. Double quotes
  /// stop word-splitting — the space in `C:/Users/Eric McClelland/` — and that
  /// is the hazard the code and its tests were written against. They do not
  /// stop EXPANSION: `$(…)`, backticks and `$VAR` are all still evaluated
  /// inside them. git hands `core.sshCommand` to a shell, so a key path
  /// containing `$(…)` ran it. Reported as GitHub #24, and proved rather than
  /// argued: a path of `/nonexistent/$(touch MARKER)key` created the marker
  /// file and ssh then reported trying to open `/nonexistent/key`.
  ///
  /// **The issue's own recommendation — pass it through `GIT_SSH_COMMAND`
  /// instead — does not fix it**, which was worth measuring before acting on:
  /// git evaluates that variable through the same shell, and the marker file
  /// appeared exactly as before.
  ///
  /// POSIX single quotes are what does fix it. Inside them NOTHING is
  /// expanded, and the one character they cannot contain is a single quote,
  /// which is closed, escaped and reopened in the standard way (`'\''`).
  /// Both forms are covered by a test that drives real git and real ssh and
  /// reads back the path ssh actually opened — which is the step the previous
  /// test said in its own comment that it could not reach.
  ///
  /// Forward slashes still, for the reason [_sshArgs] gives: a Windows path's
  /// backslashes are escape characters to the shell, and ssh on Windows takes
  /// forward slashes perfectly well.
  static String sshKeyArg(String key) {
    final path = key.trim().replaceAll('\\', '/');
    return "'${path.replaceAll("'", r"'\''")}'";
  }

  /// The ssh arguments, for the test that drives them through git.
  List<String> get debugSshArgs => _sshArgs;

  /// Arguments that make git authenticate as [token], for one invocation.
  ///
  /// The empty `credential.helper=` first is load-bearing: config helpers are
  /// a LIST, and without clearing it a system-wide manager (Git Credential
  /// Manager on Windows, osxkeychain on a Mac) answers first with a stale
  /// credential for github.com and the push fails with a confusing 403.
  /// The auth arguments, for the test that checks they actually work.
  ///
  /// Exposed because the risky part of this is SHELL QUOTING inside a config
  /// value, evaluated by whatever `sh` git found — and that is not something
  /// to be confident about by reading. A test drives `git credential fill`
  /// with exactly these and asserts the token comes back out.
  List<String> get debugAuthArgs => _authArgs;

  /// The environment those arguments need, for the same test.
  Map<String, String> get debugEnv => _env;

  /// The only place the token is ever offered. Everything else git talks to
  /// (a remote someone typed into "join", a submodule, a redirect) gets no
  /// credential at all (#63).
  static const _tokenHost = 'https://github.com';

  List<String> get _authArgs => token == null || token!.isEmpty
      ? const []
      : [
          // Both the reset and the helper are scoped to github.com, so git
          // asks nobody for a password on any other host.
          '-c', 'credential.$_tokenHost.helper=',
          // `x-access-token` as the username is GitHub's convention for
          // token-as-password; any non-empty username works, but this one is
          // what shows up in their own docs and tooling.
          '-c',
          'credential.$_tokenHost.helper=!f() { test "\$1" = get && '
              'echo username=x-access-token && '
              'echo password=\$$_tokenVar; }; f',
        ];

  /// Whether [url] is one the token may be sent to.
  static bool tokenAppliesTo(String url) => url.startsWith('$_tokenHost/');

  /// The arguments of a clone. `--` ends the options, so a URL that begins
  /// with `-` is a repository name, never an option such as `--upload-pack`.
  @visibleForTesting
  static List<String> debugCloneArgs(String url, String intoDir) =>
      ['clone', '--', url, intoDir];

  static String? _gitPath;
  static bool _looked = false;

  /// Where `git` is, or null when it is not installed.
  ///
  /// Resolved once. A machine without git is not an error — it is a machine
  /// where this feature is simply not offered.
  static Future<String?> gitExecutable() async {
    if (_looked) return _gitPath;
    _looked = true;
    for (final candidate in [
      'git',
      if (Platform.isWindows) r'C:\Program Files\Git\cmd\git.exe',
      if (Platform.isMacOS) '/usr/bin/git',
      if (Platform.isLinux) '/usr/bin/git',
    ]) {
      try {
        final r = await Process.run(candidate, ['--version']);
        if (r.exitCode == 0) return _gitPath = candidate;
      } catch (_) {
        // Not on PATH, or not executable. Try the next.
      }
    }
    return _gitPath = null;
  }

  /// For tests, which must not depend on how the machine is set up.
  static void debugSetGit(String? path) {
    _looked = true;
    _gitPath = path;
  }

  /// The environment every git call runs in.
  ///
  /// `GIT_TERMINAL_PROMPT=0` matters more than it looks. Openote's git has no
  /// terminal, so a remote that wants a password would otherwise sit waiting
  /// for input at a prompt nobody can see — the app appears to hang, and the
  /// 90-second timeout is the only thing that ends it. Off, git fails
  /// immediately with something the user can read instead.
  ///
  /// **The commit identity is Openote's own, always.** A machine that has
  /// never had git configured — which is every computer belonging to the
  /// person this app is for — refuses to commit at all: "Author identity
  /// unknown … Please tell me who you are." That is how "create and push"
  /// on a fresh Linux install created the repository (the API needs no git)
  /// and then synced nothing, forever: every cycle died at the commit step.
  /// These commits are transport records of log files, not authorship, so a
  /// fixed identity is not just a fallback — it also makes the history read
  /// the same from every device. Environment rather than `-c`, because a
  /// `pull --no-rebase` writes MERGE commits and those need an identity too.
  Map<String, String> get _env => {
        'GIT_TERMINAL_PROMPT': '0',
        'GIT_AUTHOR_NAME': 'Openote',
        'GIT_AUTHOR_EMAIL': 'openote@localhost',
        'GIT_COMMITTER_NAME': 'Openote',
        'GIT_COMMITTER_EMAIL': 'openote@localhost',
        if (token != null && token!.isNotEmpty) _tokenVar: token!,
      };

  Future<GitResult> _run(List<String> args, {Duration? timeout}) async {
    final git = await gitExecutable();
    if (git == null) {
      // stays-english: git's side of a technical line
      return const GitResult(-1, '', 'git is not installed on this device');
    }
    try {
      final r = await Process.run(git, [..._authArgs, ..._sshArgs, ...args],
              workingDirectory: dir, environment: _env)
          .timeout(timeout ?? const Duration(seconds: 90));
      return GitResult(r.exitCode, '${r.stdout}'.trim(), '${r.stderr}'.trim());
    } on ProcessException catch (e) {
      return GitResult(-1, '', e.message);
    } catch (e) {
      // A timeout is the important one: a push that is waiting for a password
      // on a terminal nobody can see would otherwise hang the app forever.
      return GitResult(-1, '', '$e');
    }
  }

  bool get exists => Directory(dir).existsSync();

  /// Is this directory already a git repository?
  bool get isRepo => Directory(p.join(dir, '.git')).existsSync();

  /// Make it one, and write the ignore rules that keep the container out.
  ///
  /// Idempotent: re-running on an existing repository refreshes the ignore
  /// file and does nothing else.
  Future<GitResult> init() async {
    if (!exists) await Directory(dir).create(recursive: true);
    if (!isRepo) {
      final r = await _run(['init']);
      if (!r.ok) return r;
      // `main`, because that is what every remote now defaults to and a
      // mismatch is the most common first-push failure.
      await _run(['symbolic-ref', 'HEAD', 'refs/heads/main']);
    }
    await File(p.join(dir, '.gitignore')).writeAsString(_gitignore);
    // COMMITTED, not merely written. Left untracked, the first pull from a
    // remote that already has one fails with "untracked working tree files
    // would be overwritten by merge" — which is what a second device joining
    // an existing notebook hits, every time, on the one operation that has to
    // work for the feature to be worth anything.
    //
    // And the result is PROPAGATED, not discarded. This used to return
    // success unconditionally, which buried the fresh-machine identity
    // failure (see [_env]) under a green light — the first symptom anyone
    // saw was a repository on GitHub with nothing in it.
    // stays-english: a commit message
    final committed = await commitAll('Openote: track this notebook');
    if (!committed.ok) return committed;
    return const GitResult(0, '', '');
  }

  /// The ignore file, written rather than assumed.
  ///
  /// `*.onote` is the load-bearing line: the container must never be committed
  /// (ADR-0006 §3). The rest are the transient files a running Openote leaves
  /// beside the logs.
  static const _gitignore = '''
# Openote — what belongs in git and what does not.
#
# The `.onote` container is a LOCAL CACHE (ADR-0006 §3): a WAL SQLite database
# rewritten on every save. Committing it would put a large opaque binary in
# every commit, and two machines pulling each other's copy is the exact
# corruption the op logs exist to prevent. The logs and blobs are append-only
# and content-addressed, so they merge without conflicts.
*.onote
*.onote-wal
*.onote-shm
*.part
.DS_Store
Thumbs.db

# Videos stay on the computer they were added to.
#
# GitHub rejects any single file over 100 MB outright, and one lecture
# recording is routinely larger than that — so a notebook that committed its
# videos would push fine until the day someone dropped a recording in, and
# then never push again. Worse, the rejection is permanent: the file is in the
# history by then, and deleting it later does not remove it from what every
# future clone downloads.
#
# The op log still records that the video is THERE, so the other device shows
# the block and says the file is missing rather than losing the reference.
# Delete this line for a notebook whose videos are small and worth syncing.
media/
''';

  /// Everything staged, committed. Returns a result whose [GitResult.noop] is
  /// true when there was nothing to commit — the common case on a timer.
  Future<GitResult> commitAll(String message) async {
    final add = await _run(['add', '-A']);
    if (!add.ok) return add;
    final status = await _run(['status', '--porcelain']);
    if (status.ok && status.stdout.isEmpty) {
      return const GitResult(0, '', '', noop: true);
    }
    return _run(['commit', '-m', message]);
  }

  /// Bring the other devices' logs in.
  ///
  /// `--no-rebase` deliberately. A rebase rewrites local commits, and these
  /// commits are append-only log data rather than a story anyone will read —
  /// a merge commit costs nothing and cannot lose a device's writes.
  ///
  /// `origin` is named rather than relying on an upstream, so the FIRST sync
  /// works: a repository that has just been created has no tracking branch and
  /// a bare `git pull` refuses.
  ///
  /// `--allow-unrelated-histories` is normally a footgun and here is exactly
  /// right. Point a second device at a notebook's remote and it starts from
  /// its own `git init`, so the two histories genuinely have no common
  /// ancestor — and their CONTENT genuinely does not overlap, because each
  /// device writes only its own append-only log and blobs are
  /// content-addressed. Without this, the second device's first push is
  /// rejected as non-fast-forward and the user is told to run git commands
  /// they should never have to know about. (Cloning avoids it too, and
  /// [clone] exists for people who join that way; this makes the other route
  /// work rather than fail.)
  Future<GitResult> pull() async => _run([
        'pull',
        '--no-rebase',
        '--no-edit',
        '--allow-unrelated-histories',
        'origin',
        // The BRANCH has to be named too, or git refuses with "you asked to
        // pull from the remote 'origin', but did not specify a branch".
        // The local branch name is the right one to send: a repository cloned
        // from a `master` remote is on `master`, and one this created is on
        // `main`. A remote that does not have it yet answers "couldn't find
        // remote ref", which reads as nothing-to-pull below.
        await currentBranch(),
      ]);

  /// The branch this working tree is on. `main` when git cannot say — a fresh
  /// repository with no commits reports nothing, and `main` is what [init]
  /// pointed HEAD at.
  Future<String> currentBranch() async {
    final r = await _run(['rev-parse', '--abbrev-ref', 'HEAD']);
    final name = r.stdout.trim();
    return (r.ok && name.isNotEmpty && name != 'HEAD') ? name : 'main';
  }

  Future<GitResult> push() => _run(['push', '-u', 'origin', 'HEAD']);

  Future<String?> remoteUrl() async {
    final r = await _run(['remote', 'get-url', 'origin']);
    return r.ok && r.stdout.isNotEmpty ? r.stdout : null;
  }

  Future<GitResult> setRemote(String url) async {
    final existing = await remoteUrl();
    return _run(existing == null
        ? ['remote', 'add', 'origin', url]
        : ['remote', 'set-url', 'origin', url]);
  }

  /// Pull, commit, push — the whole automated cycle, in the order that makes
  /// it safe.
  ///
  /// Pull FIRST so a remote change is merged before anything local is sent;
  /// pushing first and merging afterwards is what produces the rejected-push
  /// loop people associate with git sync. A failure at any step stops the
  /// cycle and is reported — a push that silently did not happen is worse
  /// than one that says so, because the user believes their notes are safe.
  Future<GitResult> syncOnce({required String message}) async {
    // stays-english: git's own words
    if (!isRepo) return const GitResult(-1, '', 'not a git repository');
    final hasRemote = await remoteUrl() != null;
    if (hasRemote) {
      final pulled = await pull();
      // A first sync has nothing to pull — no commits on the remote, or no
      // upstream because nothing has been pushed. Neither is a failure, and
      // neither must stop the commit below.
      if (!pulled.ok && !pulled.looksLikeNothingToPull) return pulled;
    }
    final committed = await commitAll(message);
    if (!committed.ok) return committed;
    if (!hasRemote) return committed;
    return push();
  }

  /// Clone a notebook someone shared — "would be good to be able to import
  /// directly using that one link".
  ///
  /// Clones into `<parent>/<name>.onotebook`, which is the layout
  /// `NotebookRef.logDirPath` expects, so the result is a notebook Openote can
  /// open by pointing at it. The container is rebuilt locally by replaying the
  /// logs; it is not in the repository and must not be.
  /// [token] authenticates a PRIVATE repository — which is what this feature
  /// creates by default, so it is the normal case rather than the exotic one.
  /// Passed through the environment exactly as [push] and [pull] pass it.
  /// [sshKey] is threaded through but **nothing passes it yet**: a clone
  /// happens before the notebook exists, so there is no per-notebook key to
  /// read and no UI asking for one. Somebody joining a notebook on a server
  /// that wants a non-default key still has to clone it by hand first.
  /// Stated here rather than left to be discovered.
  static Future<GitResult> clone(String url, String intoDir,
      {String? token, String? sshKey}) async {
    final git = await gitExecutable();
    if (git == null) {
      // stays-english: git's side of a technical line
      return const GitResult(-1, '', 'git is not installed on this device');
    }
    if (Directory(intoDir).existsSync() &&
        Directory(intoDir).listSync().isNotEmpty) {
      // stays-english: a technical line
      return GitResult(-1, '', 'There is already something at $intoDir');
    }
    // A GitSync over the target, purely to borrow the credential-helper
    // arguments and environment. Static because there is no working tree to
    // run in yet — the clone is what creates one.
    final auth = GitSync(intoDir,
        token: tokenAppliesTo(url) ? token : null, sshKey: sshKey);
    try {
      final r = await Process.run(
              git,
              [
                ...auth._authArgs,
                ...auth._sshArgs,
                ...debugCloneArgs(url, intoDir)
              ],
              environment: auth._env)
          .timeout(const Duration(minutes: 10));
      return GitResult(r.exitCode, '${r.stdout}'.trim(), '${r.stderr}'.trim());
    } catch (e) {
      return GitResult(-1, '', '$e');
    }
  }
}

class GitResult {
  const GitResult(this.exitCode, this.stdout, this.stderr, {this.noop = false});
  final int exitCode;
  final String stdout;
  final String stderr;

  /// Succeeded, and there was nothing to do.
  final bool noop;

  bool get ok => exitCode == 0;

  /// A pull that failed because there is nothing to pull YET, rather than
  /// because something is wrong.
  ///
  /// Two ordinary first-sync states produce a non-zero exit: the remote has no
  /// commits, and the local branch has no upstream because nothing has been
  /// pushed. Both are what "I have just set this up" looks like, and treating
  /// either as a failure would make the very first sync impossible.
  ///
  /// Matched on the phrases git prints, which vary by version — and
  /// deliberately NOT on "repository not found" or "permission denied". Those
  /// are real failures, and waving one through as "nothing to pull yet" would
  /// tell the user their notes were safe somewhere they had never reached.
  bool get looksLikeNothingToPull {
    final t = '$stdout $stderr'.toLowerCase();
    return t.contains("couldn't find remote ref") ||
        t.contains('no such ref') ||
        t.contains('no tracking information') ||
        t.contains('you are not currently on a branch') ||
        t.contains('no commits yet');
  }

  /// What to show the user. Git puts most of what matters on stderr.
  String get message =>
      stderr.isNotEmpty ? stderr : (stdout.isNotEmpty ? stdout : 'failed');
}

/// Whether git's [raw] words say the sign-in was refused or missing.
bool isGitSignInFailure(String raw) {
  final t = raw.toLowerCase();
  return t.contains('terminal prompts disabled') ||
      t.contains('could not read username') ||
      t.contains('could not read password') ||
      t.contains('authentication failed') ||
      t.contains('permission denied') ||
      t.contains('403');
}

/// Turn git's own words into the user's next step.
///
/// The field case (Eric, Linux, 2026-08-10): a joined PUBLIC notebook pulls
/// anonymously and beautifully — and then the first push says "could not
/// read Username for 'https://github.com': terminal prompts disabled",
/// because the GitHub token lives per-machine (deliberately: it is never
/// written into the repository) and this machine has none. The raw stderr
/// is accurate and useless; what the user needs is WHERE the fix is.
String friendlyGitFailure(String raw, {required bool connected, L? words}) {
  if (isGitSignInFailure(raw)) {
    final l = words ?? onoteStrings(null);
    return connected ? l.gitTokenExpired : l.gitNeedsToken;
  }
  return raw.split('\n').first;
}

/// Whether a notebook's `.git` folder can go, and removing it.
///
/// The owner's rule (30 Dec 2026): once Git sync is off the leftover history
/// should clear by itself, as long as nothing important is lost. "Nothing
/// important" is decided here, and every doubt answers [GitLeftover.keep]:
/// the folder is only ever removed when Openote made it, nothing in it is
/// missing from Openote's own history, and nothing in it is waiting to be
/// pushed.
enum GitLeftover {
  /// Safe to remove.
  clear,

  /// Kept, because it is not Openote's own, holds unpushed work, or the
  /// answer could not be worked out.
  keep,

  /// There is no `.git` folder.
  none,
}

extension GitLeftovers on GitSync {
  /// Judge the `.git` folder. Only reads; nothing is changed.
  Future<GitLeftover> leftoverVerdict() async {
    final gitDir = Directory(p.join(dir, '.git'));
    if (FileSystemEntity.typeSync(gitDir.path, followLinks: false) ==
        FileSystemEntityType.notFound) {
      return GitLeftover.none;
    }
    // A real folder only: a `.git` file points at a repository somewhere
    // else, which is the person's own setup.
    if (FileSystemEntity.typeSync(gitDir.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      return GitLeftover.keep;
    }
    // Made by Openote: the ignore file it writes on turning sync on.
    final ignore = File(p.join(dir, '.gitignore'));
    try {
      if (!ignore.existsSync() ||
          !ignore.readAsStringSync().startsWith('# Openote')) {
        return GitLeftover.keep;
      }
    } catch (_) {
      return GitLeftover.keep;
    }
    // Every commit is Openote's. A commit by anyone else means the person
    // has used this folder themselves.
    final log = await _run(['log', '--all', '--format=%ae']);
    if (!log.ok) return GitLeftover.keep;
    final authors = log.stdout.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty);
    if (authors.any((a) => a != 'openote@localhost')) return GitLeftover.keep;
    // No stashed work.
    final stash = await _run(['stash', 'list']);
    if (!stash.ok || stash.stdout.trim().isNotEmpty) return GitLeftover.keep;
    // Nothing waiting to be pushed: every commit is on a remote branch.
    // With no remote that is only true of an empty history.
    final remote = await _run(['remote']);
    if (!remote.ok) return GitLeftover.keep;
    final unpushed = await _run(['rev-list', '--all', '--not', '--remotes']);
    if (!unpushed.ok) return GitLeftover.keep;
    final hasRemote = remote.stdout.trim().isNotEmpty;
    final hasCommits = authors.isNotEmpty;
    if (hasCommits && unpushed.stdout.trim().isNotEmpty) {
      // No remote, or not pushed. A history that only Git holds is only safe
      // to drop when the files in it are all still in the notebook folder.
      if (hasRemote) return GitLeftover.keep;
    }
    // Every file the history knows is still in the folder, so the history
    // holds nothing the notebook has not. The one exception is a picture or
    // file in `blobs/`: those are content-addressed and the notebook's own
    // log records deleting them.
    final gone = await _run(['diff', '--name-only', '--diff-filter=D', 'HEAD']);
    if (!gone.ok) return GitLeftover.keep;
    for (final f in gone.stdout.split('\n').map((e) => e.trim())) {
      if (f.isEmpty) continue;
      if (!f.startsWith('blobs/')) return GitLeftover.keep;
    }
    // Files that only older commits held (renamed or removed before).
    final everything = await _run(['log', '--all', '--name-only', '--format=']);
    if (!everything.ok) return GitLeftover.keep;
    final seen = <String>{};
    for (final raw in everything.stdout.split('\n')) {
      final f = raw.trim();
      if (f.isEmpty || !seen.add(f)) continue;
      if (f.startsWith('blobs/')) continue;
      if (!File(p.join(dir, f)).existsSync()) return GitLeftover.keep;
    }
    return GitLeftover.clear;
  }

  /// Remove the `.git` folder when [leftoverVerdict] says it is safe.
  /// Returns the bytes freed, or null when it was kept.
  Future<int?> clearLeftover() async {
    if (await leftoverVerdict() != GitLeftover.clear) return null;
    final gitDir = Directory(p.join(dir, '.git'));
    var bytes = 0;
    try {
      for (final e in gitDir.listSync(recursive: true, followLinks: false)) {
        if (e is File) bytes += e.lengthSync();
      }
    } catch (_) {}
    try {
      gitDir.deleteSync(recursive: true);
    } catch (_) {
      if (Platform.isWindows) {
        // Git marks its object files read-only, which Windows will not delete.
        try {
          await Process.run('attrib', ['-R', '${gitDir.path}\\*', '/S', '/D']);
          gitDir.deleteSync(recursive: true);
        } catch (_) {
          return null;
        }
      } else {
        return null;
      }
    }
    return gitDir.existsSync() ? null : bytes;
  }
}
